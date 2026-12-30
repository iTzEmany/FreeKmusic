# Storico della documentazione

Archivio di ciò che è chiuso. **Non si aggiorna più**; le fasi chiuse nuove si spostano qui (da `docs/fasi/` a `docs/storico/fasi/`, con `git mv`). La documentazione viva è in [`../00-INDICE.md`](../00-INDICE.md).

## Cosa c'è
| Percorso | Contenuto |
|---|---|
| `fasi/` | Un file per fase (281 file): obiettivo, task, verifiche, note di deviazione. Tabella sotto. |
| `13-idee-future.md` | Idee raccolte per dopo (le nuove stanno in [`../ideas.md`](../ideas.md)). |
| `feature/` | Specifiche di feature (anche le sei della 1.9.0: azioni complete, «Continua qui», libreria e regole, offline, podcast, trasloco, con i loro mockup `mockup-*`), (requisiti R-…, rischi K-…) che hanno originato le fasi: streaming, arricchimento, riconoscimento, Jam a distanza, Jam della cassa, link e Shazam, libreria leggera, karaoke e Cerca con le classifiche (con l'analisi su Google Drive e i mockup HTML). |
| `refactor/` | Analisi, mockup, misure e rete di sicurezza dei refactor (`ui-fluida`, `superfici-e-ricerca`, `grande-revisione` per le fasi 135-147, `giro-dicembre` per le fasi 230-239 (analisi, misure finali ed «Esito», mockup in `mockup/`), `giro-natale` per le fasi 243-258 (stessa struttura), `libreria-e-ricerca` per le fasi 259-272 (richiesta, analisi con «Esito», misure, mockup in `mockup/`), `audit-completo` per le fasi 181-229 con i suoi mockup in `mockup/`, …). |
| `superpowers/` | Piani e specifiche di lavoro di agenti (identità «anello» e simili). |
| `PROGRESS.md` | Registro globale dell'avanzamento fino alla fase 116, con le «Note di deviazione» e i «Pacchetti approvati». |
| `misure-e-risparmio-agenti.md` | Stime misurate e risparmio di token del profilo dell'agente (fasi 45-161), tolti da `.claude/pilot.md` nella fase 228. |
| `02-architettura.md`, `03-modello-dati.md` | Vecchia architettura e modello dati: sostituiti da [`../architettura/`](../architettura/00-panoramica.md). |
| `04-specifiche-da-python.md` | Specifiche della vecchia app Python da portare (portate). |
| `gotchas.md` | Trappole raccolte: ora stanno nelle sezioni «Trappole» dei documenti d'area. |
| `handoff.md`, `audit-ui-anello.md` | Passaggio di consegne e audit di un momento passato. |

## Come cercare
- Per una decisione: `docs/decisioni.md` (indice per area in cima), poi la fase citata qui sotto.
- Per un termine: `grep -ril "<termine>" docs/storico` (o `git log -S"<termine>" -- docs`); la storia dei file spostati si segue con `git log --follow <percorso>`.
- Una fase si trova per numero nella tabella; i riferimenti `D-xxx`, `R-xxx`, `F-xxx` rimandano al registro e alle specifiche in `feature/`.

## Fasi
| Fase | Titolo | File |
|---|---|---|
| 0 | Setup | [`fase-0-setup.md`](fasi/fase-0-setup.md) |
| 1 | Dati e scansione | [`fase-1-dati-e-scansione.md`](fasi/fase-1-dati-e-scansione.md) |
| 2 | Player | [`fase-2-player.md`](fasi/fase-2-player.md) |
| 3 | Interfaccia | [`fase-3-interfaccia.md`](fasi/fase-3-interfaccia.md) |
| 4 | Funzioni libreria | [`fase-4-funzioni-libreria.md`](fasi/fase-4-funzioni-libreria.md) |
| 5 | Online | [`fase-5-online.md`](fasi/fase-5-online.md) |
| 6 | Condivisione lan | [`fase-6-condivisione-lan.md`](fasi/fase-6-condivisione-lan.md) |
| 7 | Rifinitura | [`fase-7-rifinitura.md`](fasi/fase-7-rifinitura.md) |
| 8 | Jam | [`fase-8-jam.md`](fasi/fase-8-jam.md) |
| 9 | Jam multi | [`fase-9-jam-multi.md`](fasi/fase-9-jam-multi.md) |
| 10 | Jam sincronia | [`fase-10-jam-sincronia.md`](fasi/fase-10-jam-sincronia.md) |
| 11 | Interfaccia nuova | [`fase-11-interfaccia-nuova.md`](fasi/fase-11-interfaccia-nuova.md) |
| 12 | Import csv | [`fase-12-import-csv.md`](fasi/fase-12-import-csv.md) |
| 13 | Backup export | [`fase-13-backup-export.md`](fasi/fase-13-backup-export.md) |
| 14 | Download robusti | [`fase-14-download-robusti.md`](fasi/fase-14-download-robusti.md) |
| 15 | Importazione 2 | [`fase-15-importazione-2.md`](fasi/fase-15-importazione-2.md) |
| 16 | Ci test | [`fase-16-ci-test.md`](fasi/fase-16-ci-test.md) |
| 17 | Riproduzione | [`fase-17-riproduzione.md`](fasi/fase-17-riproduzione.md) |
| 18 | Gapless crossfade | [`fase-18-gapless-crossfade.md`](fasi/fase-18-gapless-crossfade.md) |
| 19 | Interfaccia | [`fase-19-interfaccia.md`](fasi/fase-19-interfaccia.md) |
| 20 | Libreria intelligente | [`fase-20-libreria-intelligente.md`](fasi/fase-20-libreria-intelligente.md) |
| 21 | Pulizia tag | [`fase-21-pulizia-tag.md`](fasi/fase-21-pulizia-tag.md) |
| 22 | Nuove fonti | [`fase-22-nuove-fonti.md`](fasi/fase-22-nuove-fonti.md) |
| 23 | Podcast | [`fase-23-podcast.md`](fasi/fase-23-podcast.md) |
| 24 | Dispositivi fidati | [`fase-24-dispositivi-fidati.md`](fasi/fase-24-dispositivi-fidati.md) |
| 25 | Android esteso | [`fase-25-android-esteso.md`](fasi/fase-25-android-esteso.md) |
| 26 | Distribuzione | [`fase-26-distribuzione.md`](fasi/fase-26-distribuzione.md) |
| 27 | Selezione ordinata e tema libero | [`fase-27-selezione-ordinata-e-tema-libero.md`](fasi/fase-27-selezione-ordinata-e-tema-libero.md) |
| 28 | Misure | [`fase-28-misure.md`](fasi/fase-28-misure.md) |
| 28 | Prestazioni e fluidita | [`fase-28-prestazioni-e-fluidita.md`](fasi/fase-28-prestazioni-e-fluidita.md) |
| 30 | Pagina artista | [`fase-30-pagina-artista.md`](fasi/fase-30-pagina-artista.md) |
| 31 | Shuffle plus | [`fase-31-shuffle-plus.md`](fasi/fase-31-shuffle-plus.md) |
| 32 | Ricerca intelligente | [`fase-32-ricerca-intelligente.md`](fasi/fase-32-ricerca-intelligente.md) |
| 33 | Radio | [`fase-33-radio.md`](fasi/fase-33-radio.md) |
| 34 | Nuove uscite | [`fase-34-nuove-uscite.md`](fasi/fase-34-nuove-uscite.md) |
| 35 | Secondo parere ytm | [`fase-35-secondo-parere-ytm.md`](fasi/fase-35-secondo-parere-ytm.md) |
| 36 | Deezer ed exportify | [`fase-36-deezer-ed-exportify.md`](fasi/fase-36-deezer-ed-exportify.md) |
| 37 | Metadati che viaggiano | [`fase-37-metadati-che-viaggiano.md`](fasi/fase-37-metadati-che-viaggiano.md) |
| 38 | Rete ui fluida | [`fase-38-rete-ui-fluida.md`](fasi/fase-38-rete-ui-fluida.md) |
| 39 | Fluidita | [`fase-39-fluidita.md`](fasi/fase-39-fluidita.md) |
| 40 | Accessibilita e token | [`fase-40-accessibilita-e-token.md`](fasi/fase-40-accessibilita-e-token.md) |
| 41 | Mattoni condivisi | [`fase-41-mattoni-condivisi.md`](fasi/fase-41-mattoni-condivisi.md) |
| 42 | Livelli e tipi | [`fase-42-livelli-e-tipi.md`](fasi/fase-42-livelli-e-tipi.md) |
| 43 | Nuovo aspetto | [`fase-43-nuovo-aspetto.md`](fasi/fase-43-nuovo-aspetto.md) |
| 44 | Chiusura ui fluida | [`fase-44-chiusura-ui-fluida.md`](fasi/fase-44-chiusura-ui-fluida.md) |
| 45 | Cache streaming | [`fase-45-cache-streaming.md`](fasi/fase-45-cache-streaming.md) |
| 46 | Streaming ricerca | [`fase-46-streaming-ricerca.md`](fasi/fase-46-streaming-ricerca.md) |
| 47 | Jam online | [`fase-47-jam-online.md`](fasi/fase-47-jam-online.md) |
| 48 | Shuffle tre stati | [`fase-48-shuffle-tre-stati.md`](fasi/fase-48-shuffle-tre-stati.md) |
| 49 | Artisti ospiti | [`fase-49-artisti-ospiti.md`](fasi/fase-49-artisti-ospiti.md) |
| 50 | Dati e fonti crediti | [`fase-50-dati-e-fonti-crediti.md`](fasi/fase-50-dati-e-fonti-crediti.md) |
| 51 | Crediti a schermo | [`fase-51-crediti-a-schermo.md`](fasi/fase-51-crediti-a-schermo.md) |
| 52 | Testo e curiosita | [`fase-52-testo-e-curiosita.md`](fasi/fase-52-testo-e-curiosita.md) |
| 53 | Completamento e registro | [`fase-53-completamento-e-registro.md`](fasi/fase-53-completamento-e-registro.md) |
| 54 | Copertina a mano | [`fase-54-copertina-a-mano.md`](fasi/fase-54-copertina-a-mano.md) |
| 55 | Misura streaming | [`fase-55-misura-streaming.md`](fasi/fase-55-misura-streaming.md) |
| 56 | Partenza da url | [`fase-56-partenza-da-url.md`](fasi/fase-56-partenza-da-url.md) |
| 57 | Coda e transizioni | [`fase-57-coda-e-transizioni.md`](fasi/fase-57-coda-e-transizioni.md) |
| 58 | Rete jam ricerca | [`fase-58-rete-jam-ricerca.md`](fasi/fase-58-rete-jam-ricerca.md) |
| 59 | Player e seek | [`fase-59-player-e-seek.md`](fasi/fase-59-player-e-seek.md) |
| 60 | Ricerca e dock | [`fase-60-ricerca-e-dock.md`](fasi/fase-60-ricerca-e-dock.md) |
| 61 | Fogli ovunque | [`fase-61-fogli-ovunque.md`](fasi/fase-61-fogli-ovunque.md) |
| 62 | Home aggiunti | [`fase-62-home-aggiunti.md`](fasi/fase-62-home-aggiunti.md) |
| 63 | Jam come player | [`fase-63-jam-come-player.md`](fasi/fase-63-jam-come-player.md) |
| 64 | Chiusura jam ricerca | [`fase-64-chiusura-jam-ricerca.md`](fasi/fase-64-chiusura-jam-ricerca.md) |
| 65 | Rilievi jam | [`fase-65-rilievi-jam.md`](fasi/fase-65-rilievi-jam.md) |
| 66 | Coda insieme | [`fase-66-coda-insieme.md`](fasi/fase-66-coda-insieme.md) |
| 67 | Jam della cassa | [`fase-67-jam-della-cassa.md`](fasi/fase-67-jam-della-cassa.md) |
| 68 | Scoperta e chiusura jam | [`fase-68-scoperta-e-chiusura-jam.md`](fasi/fase-68-scoperta-e-chiusura-jam.md) |
| 69 | Fondamenta jam distanza | [`fase-69-fondamenta-jam-distanza.md`](fasi/fase-69-fondamenta-jam-distanza.md) |
| 69a | Coda arricchimento | [`fase-69a-coda-arricchimento.md`](fasi/fase-69a-coda-arricchimento.md) |
| 69b | Arricchimento unico | [`fase-69b-arricchimento-unico.md`](fasi/fase-69b-arricchimento-unico.md) |
| 69c | Fondamenta riconoscimento | [`fase-69c-fondamenta-riconoscimento.md`](fasi/fase-69c-fondamenta-riconoscimento.md) |
| 69d | Cascata riconoscimento | [`fase-69d-cascata-riconoscimento.md`](fasi/fase-69d-cascata-riconoscimento.md) |
| 69e | Correzioni e cover | [`fase-69e-correzioni-e-cover.md`](fasi/fase-69e-correzioni-e-cover.md) |
| 70 | Ponte jam distanza | [`fase-70-ponte-jam-distanza.md`](fasi/fase-70-ponte-jam-distanza.md) |
| 71 | Coda remota | [`fase-71-coda-remota.md`](fasi/fase-71-coda-remota.md) |
| 72 | Bluetooth e amici | [`fase-72-bluetooth-e-amici.md`](fasi/fase-72-bluetooth-e-amici.md) |
| 73 | Chiusura jam distanza | [`fase-73-chiusura-jam-distanza.md`](fasi/fase-73-chiusura-jam-distanza.md) |
| 74 | Coda jam e rifinitura | [`fase-74-coda-jam-e-rifinitura.md`](fasi/fase-74-coda-jam-e-rifinitura.md) |
| 75 | Arricchimento stream | [`fase-75-arricchimento-stream.md`](fasi/fase-75-arricchimento-stream.md) |
| 76 | Suggeriti veloci | [`fase-76-suggeriti-veloci.md`](fasi/fase-76-suggeriti-veloci.md) |
| 77 | Rete e componenti | [`fase-77-rete-e-componenti.md`](fasi/fase-77-rete-e-componenti.md) |
| 78 | Home radio statistiche | [`fase-78-home-radio-statistiche.md`](fasi/fase-78-home-radio-statistiche.md) |
| 79 | Libreria e tutti i brani | [`fase-79-libreria-e-tutti-i-brani.md`](fasi/fase-79-libreria-e-tutti-i-brani.md) |
| 80 | Cerca online e generi | [`fase-80-cerca-online-e-generi.md`](fasi/fase-80-cerca-online-e-generi.md) |
| 81 | Player e streaming | [`fase-81-player-e-streaming.md`](fasi/fase-81-player-e-streaming.md) |
| 82 | Registro e revisione | [`fase-82-registro-e-revisione.md`](fasi/fase-82-registro-e-revisione.md) |
| 83 | Chiusura uso quotidiano | [`fase-83-chiusura-uso-quotidiano.md`](fasi/fase-83-chiusura-uso-quotidiano.md) |
| 84 | Broker e debito jam | [`fase-84-broker-e-debito-jam.md`](fasi/fase-84-broker-e-debito-jam.md) |
| 85 | Debito review 83 | [`fase-85-debito-review-83.md`](fasi/fase-85-debito-review-83.md) |
| 86 | Jam media | [`fase-86-jam-media.md`](fasi/fase-86-jam-media.md) |
| 87 | Rete superfici | [`fase-87-rete-superfici.md`](fasi/fase-87-rete-superfici.md) |
| 88 | Ritocchi rapidi | [`fase-88-ritocchi-rapidi.md`](fasi/fase-88-ritocchi-rapidi.md) |
| 89 | Dock e sezioni | [`fase-89-dock-e-sezioni.md`](fasi/fase-89-dock-e-sezioni.md) |
| 90 | Intestazioni che scorrono | [`fase-90-intestazioni-che-scorrono.md`](fasi/fase-90-intestazioni-che-scorrono.md) |
| 91 | Ordinamenti e playlist | [`fase-91-ordinamenti-e-playlist.md`](fasi/fase-91-ordinamenti-e-playlist.md) |
| 92 | Cerca libreria e artisti | [`fase-92-cerca-libreria-e-artisti.md`](fasi/fase-92-cerca-libreria-e-artisti.md) |
| 93 | Dati per i filtri | [`fase-93-dati-per-i-filtri.md`](fasi/fase-93-dati-per-i-filtri.md) |
| 94 | Playlist intelligenti | [`fase-94-playlist-intelligenti.md`](fasi/fase-94-playlist-intelligenti.md) |
| 95 | Artisti uniti | [`fase-95-artisti-uniti.md`](fasi/fase-95-artisti-uniti.md) |
| 96 | Podcast scopri | [`fase-96-podcast-scopri.md`](fasi/fase-96-podcast-scopri.md) |
| 97 | Chiusura superfici | [`fase-97-chiusura-superfici.md`](fasi/fase-97-chiusura-superfici.md) |
| 98 | Rete ascolto | [`fase-98-rete-ascolto.md`](fasi/fase-98-rete-ascolto.md) |
| 99 | Debito artisti | [`fase-99-debito-artisti.md`](fasi/fase-99-debito-artisti.md) |
| 100 | Coda simili artista | [`fase-100-coda-simili-artista.md`](fasi/fase-100-coda-simili-artista.md) |
| 101 | Non mi piace | [`fase-101-non-mi-piace.md`](fasi/fase-101-non-mi-piace.md) |
| 102 | Podcast senza iscrizione | [`fase-102-podcast-senza-iscrizione.md`](fasi/fase-102-podcast-senza-iscrizione.md) |
| 103 | Testi e memoria | [`fase-103-testi-e-memoria.md`](fasi/fase-103-testi-e-memoria.md) |
| 104 | Daylist | [`fase-104-daylist.md`](fasi/fase-104-daylist.md) |
| 105 | Chiusura ascolto | [`fase-105-chiusura-ascolto.md`](fasi/fase-105-chiusura-ascolto.md) |
| 106 | Testi traslitterati | [`fase-106-testi-traslitterati.md`](fasi/fase-106-testi-traslitterati.md) |
| 107 | Rete coda libreria | [`fase-107-rete-coda-libreria.md`](fasi/fase-107-rete-coda-libreria.md) |
| 108 | Coda blocco utente | [`fase-108-coda-blocco-utente.md`](fasi/fase-108-coda-blocco-utente.md) |
| 109 | Titoli che scorrono | [`fase-109-titoli-che-scorrono.md`](fasi/fase-109-titoli-che-scorrono.md) |
| 110 | Libreria e playlist | [`fase-110-libreria-e-playlist.md`](fasi/fase-110-libreria-e-playlist.md) |
| 111 | Pausa volume zero | [`fase-111-pausa-volume-zero.md`](fasi/fase-111-pausa-volume-zero.md) |
| 112 | Link in cerca | [`fase-112-link-in-cerca.md`](fasi/fase-112-link-in-cerca.md) |
| 113 | Chiusura coda libreria | [`fase-113-chiusura-coda-libreria.md`](fasi/fase-113-chiusura-coda-libreria.md) |
| 114 | Link spotify deezer | [`fase-114-link-spotify-deezer.md`](fasi/fase-114-link-spotify-deezer.md) |
| 115 | Salva e condividi | [`fase-115-salva-e-condividi.md`](fasi/fase-115-salva-e-condividi.md) |
| 116 | Brani da shazam | [`fase-116-brani-da-shazam.md`](fasi/fase-116-brani-da-shazam.md) |
| 117 | Ripristino completo | [`fase-117-ripristino-completo.md`](fasi/fase-117-ripristino-completo.md) |
| 118 | Guardrail e correzioni | [`fase-118-guardrail-e-correzioni.md`](fasi/fase-118-guardrail-e-correzioni.md) |
| 119 | Ritocchi e 1.6.0 | [`fase-119-ritocchi-e-1-6-0.md`](fasi/fase-119-ritocchi-e-1-6-0.md) |
| 120 | CI Windows | [`fase-120-ci-windows.md`](fasi/fase-120-ci-windows.md) |
| 121 | Test di sistema | [`fase-121-test-di-sistema.md`](fasi/fase-121-test-di-sistema.md) |
| 122 | CI di tutti i sistemi | [`fase-122-ci-tutti-i-sistemi.md`](fasi/fase-122-ci-tutti-i-sistemi.md) |
| 123 | Tasti, notifica e licenza | [`fase-123-tasti-e-notifica.md`](fasi/fase-123-tasti-e-notifica.md) |
| 124 | Cerca con le classifiche | [`fase-124-cerca-classifiche.md`](fasi/fase-124-cerca-classifiche.md) |
| 125 | Libreria in streaming (base) | [`fase-125-libreria-in-streaming.md`](fasi/fase-125-libreria-in-streaming.md) |
| 126 | Libreria leggera: SD, qualità, «Libera spazio», backup | [`fase-126-libreria-spazio-e-backup.md`](fasi/fase-126-libreria-spazio-e-backup.md) |
| 127 | Karaoke col filtro in tempo reale | [`fase-127-karaoke-filtro.md`](fasi/fase-127-karaoke-filtro.md) |
| 128 | Karaoke «Alta qualità» (Spleeter sul telefono) | [`fase-128-karaoke-alta-qualita.md`](fasi/fase-128-karaoke-alta-qualita.md) |
| 129 | Karaoke nella Jam | [`fase-129-karaoke-jam.md`](fasi/fase-129-karaoke-jam.md) |
| 130 | Karaoke solo con il modello AI, voce regolabile | [`fase-130-karaoke-solo-ai.md`](fasi/fase-130-karaoke-solo-ai.md) |
| 131 | Video karaoke | [`fase-131-video-karaoke.md`](fasi/fase-131-video-karaoke.md) |
| 132 | Aggiornamento dall'app | [`fase-132-aggiornamento-dall-app.md`](fasi/fase-132-aggiornamento-dall-app.md) |
| 133 | Rilascio 1.6.3 | [`fase-133-rilascio-1-6-3.md`](fasi/fase-133-rilascio-1-6-3.md) |
| 134 | Rilascio 1.6.4 (Linux su glibc 2.39) | [`fase-134-rilascio-1-6-4.md`](fasi/fase-134-rilascio-1-6-4.md) |
| 135 | Riproduzione affidabile (#210) | [`fase-135-riproduzione-affidabile.md`](fasi/fase-135-riproduzione-affidabile.md) |
| 136 | Arricchimento unico e leggero (#212) | [`fase-136-arricchimento-unico.md`](fasi/fase-136-arricchimento-unico.md) |
| 137 | Backup, ripristino, aggiornamento (#214) | [`fase-137-backup-ripristino-aggiornamento.md`](fasi/fase-137-backup-ripristino-aggiornamento.md) |
| 138 | Ritocchi di UI (#215) | [`fase-138-ritocchi-ui.md`](fasi/fase-138-ritocchi-ui.md) |
| 139 | Stato vivo del brano e download (#216) | [`fase-139-stato-brano-download.md`](fasi/fase-139-stato-brano-download.md) |
| 140 | Streaming per prima (#217) | [`fase-140-streaming-per-prima.md`](fasi/fase-140-streaming-per-prima.md) |
| 141 | Collezioni: preferiti di album e playlist, testata a icone, scorrimento (#218) | [`fase-141-collezioni.md`](fasi/fase-141-collezioni.md) |
| 142 | Home: Riprendi a griglia, Nuove uscite, daylist con il suo contesto (#219) | [`fase-142-riprendi-a-griglia.md`](fasi/fase-142-riprendi-a-griglia.md) |
| 143 | Registro e segnalazioni: Ferma/Annulla tutto, Segnala, invio anonimo tramite Worker (#220) | [`fase-143-registro-e-segnalazioni.md`](fasi/fase-143-registro-e-segnalazioni.md) |
| 144 | Modelli e dizionari: catalogo unico, pagina con scarica ed elimina (#221) | [`fase-144-modelli-e-dizionari.md`](fasi/fase-144-modelli-e-dizionari.md) |
| 145 | Condivisione esterna: Condividi con il foglio di sistema, pagina su Pages, App Link (#222) | [`fase-145-condivisione-esterna.md`](fasi/fase-145-condivisione-esterna.md) |
| 146 | Sincronizzazione tra dispositivi: tombstone v24, «Mio dispositivo», sync firmato con cancellazioni fra i dispositivi miei (#223) | [`fase-146-sincronizzazione-dispositivi.md`](fasi/fase-146-sincronizzazione-dispositivi.md) |
| 147 | Verifica finale sul telefono e misure della grande revisione (parte documentale fatta; prove L1-L7 mai eseguite, 18 caselle aperte) | [`fase-147-verifica-finale.md`](fasi/fase-147-verifica-finale.md) |
| 148 | Video karaoke nella Jam (codice consegnato in 1.7.0, D-710; resta una prova a vista) | [`fase-148-video-karaoke-nella-jam.md`](fasi/fase-148-video-karaoke-nella-jam.md) |
| 149 | Novità dell'aggiornamento e scheda di condivisione: pagine «Aggiornamento disponibile» e «Aggiornata alla X», release-notes, scheda PNG con QR, link per i brani locali (v25, FK2) (#233) | [`fase-149-novita-e-scheda-di-condivisione.md`](fasi/fase-149-novita-e-scheda-di-condivisione.md) |
| 150 | Rete del refactor desktop-e-coerenza: caratterizzazione di home, player, barra desktop, liste, fogli, scorciatoie, gesti del telefono; goldens a 1000/1440/1920 (27 + 6 telefono); accessibilità desktop | [`fase-150-rete-del-refactor-desktop-e-coerenza.md`](fasi/fase-150-rete-del-refactor-desktop-e-coerenza.md) |
| 151 | Test di sistema desktop: `desktop_flow_test.dart` sotto Xvfb e job `integration-linux` non bloccante (D-733) | [`fase-151-test-di-sistema-desktop.md`](fasi/fase-151-test-di-sistema-desktop.md) |
| 152 | Token e componenti comuni: `textMuted` più chiaro, `SectionHeader` ad altezza fissa, catalogo azione → icona → testo, `EmptyState` con icona e azione | [`fase-152-token-e-componenti-comuni.md`](fasi/fase-152-token-e-componenti-comuni.md) |
| 153 | Home del telefono: Riprendi ad anello con 8 ascolti misti, Nuove uscite con anteprima, pagina Playlist senza FAB, scorciatoie uguali in Home e Libreria | [`fase-153-home-del-telefono.md`](fasi/fase-153-home-del-telefono.md) |
| 160 | Pacchetto e arricchimento: flatpak sul runtime 25.08 (codecs-extra), avviso sulla cartella dati, comando flatpak install dopo il download, curiosità che rispettano la pausa di MusicBrainz, versione F-Droid dal pubspec | [`fase-160-pacchetto-e-arricchimento.md`](fasi/fase-160-pacchetto-e-arricchimento.md) |
| 154 | Player e collezioni: cuore sempre presente (anche in streaming), stesse azioni base nei tre player, Modalità auto nel ⋮, cuore di collezione accanto a Condividi, testata unica per album e playlist online | [`fase-154-player-e-collezioni.md`](fasi/fase-154-player-e-collezioni.md) |
| 155 | Menu e dialoghi da PC: menu al puntatore con clic destro e ⋮ (brani locali e online, album, artista, playlist), tastiera, fogli che diventano dialoghi alti quanto il contenuto | [`fase-155-menu-e-dialoghi-da-pc.md`](fasi/fase-155-menu-e-dialoghi-da-pc.md) |
| 156 | Liste e libreria da PC: tabella unica dei brani con intestazioni che ordinano, Ctrl/Maiusc+clic ovunque, Libreria con schede, griglia e densità ricordate, scaffali di Cerca con frecce e rotella, testata orizzontale | [`fase-156-liste-e-libreria-da-pc.md`](fasi/fase-156-liste-e-libreria-da-pc.md) |
| 157 | Schermate da PC: telaio di pagina comune, home a 12 colonne, player a tutto schermo, pannello destro ricordato, impostazioni senza opzioni da telefono, schermate di ascolto nel telaio, anello di focus; correzioni della prova dal vivo (D-746) | [`fase-157-schermate-da-pc.md`](fasi/fase-157-schermate-da-pc.md) |
| 158 | Comodità del PC senza pacchetti: tasti laterali del mouse, istanza unica con «Apri con», titolo della finestra col brano (#237), scorciatoie nuove da una tabella unica con la finestra «?» e l'elenco nelle Impostazioni | [`fase-158-comodita-del-pc-senza-pacchetti.md`](fasi/fase-158-comodita-del-pc-senza-pacchetti.md) |
| 159 | Comodità del PC con pacchetti: Flutter 3.47.9 (#244), finestra ricordata (window_manager), chiusura nella barra di sistema (tray_manager), trascinamento di file (desktop_drop), tutti su nativeapi | [`fase-159-comodita-del-pc-con-pacchetti.md`](fasi/fase-159-comodita-del-pc-con-pacchetti.md) |
| 161 | Verifica finale del refactor desktop-e-coerenza: metriche di arrivo (RSS fuori soglia, motivata), confronto con i mockup, archivio nello storico, correzioni (caricamento interrotto, scaffale a 1000 px, ⋮ del player) | [`fase-161-verifica-finale-del-refactor.md`](fasi/fase-161-verifica-finale-del-refactor.md) |
| 162 | Casuale delle playlist (normali e intelligenti) salvato per id nelle impostazioni: sopravvive a riavvio, modifiche e ordinamento; fuori da sync e ripristino | [`fase-162-casuale-salvato-playlist.md`](fasi/fase-162-casuale-salvato-playlist.md) |
| 163 | «Aggiungi alla playlist» a più playlist: foglio a scelta multipla con ricerca e «Crea «…»» (mockup A), etichetta di download `addto:3,7`, un risultato online in più playlist con un'azione | [`fase-163-aggiungi-a-piu-playlist.md`](fasi/fase-163-aggiungi-a-piu-playlist.md) |
| 164 | Brani simili che non hai nelle playlist intelligenti (regole verificate sui risultati online, interruttore per playlist) e chiusura del refactor «playlist-aggiungi-e-casuale» con le prove su Linux e Redmi | [`fase-164-brani-simili-playlist-intelligenti.md`](fasi/fase-164-brani-simili-playlist-intelligenti.md) |
| 165 | «Invia a un dispositivo» di una playlist manda tutti i brani che possono viaggiare (anche gli streaming YouTube salvati) e dice quanti sono partiti e perché gli altri no | [`fase-165-invia-playlist-tutti-i-brani.md`](fasi/fase-165-invia-playlist-tutti-i-brani.md) |
| 166 | [La playlist arriva come playlist](fasi/fase-166-playlist-arriva-come-playlist.md) | Campo `playlist` nell'offerta, righe ombra non salvate, parti da 500 raggruppate; il ricevente crea la playlist nell'ordine del mittente |
| 167 | Rete di sicurezza del refactor «karaoke-casuale»: test di caratterizzazione di sessione dei simili, regole karaoke, giro del casuale e coda salvata (nessun codice di prodotto) | [`fase-167-rete-karaoke-casuale.md`](fasi/fase-167-rete-karaoke-casuale.md) |
| 168 | [Coda karaoke](fasi/fase-168-coda-karaoke.md) | Dopo un video karaoke la coda si riempie di karaoke dei brani simili all'originale; regola unica «è karaoke» sul titolo |
| 169 | [«Casuale su tutto» mai spento](fasi/fase-169-casuale-su-tutto-mai-spento.md) | Il casuale della Home non si spegne (pulsante, barra, MPRIS), funzione unica del giro, chiave della lista salvata e ripristinata |
| 171 | [«Continua qui»: manda e prendi](fasi/fase-171-continua-qui-manda-e-prendi.md) | Rotte `/continue` fra dispositivi miei: l’arrivo riparte con brano, posizione, coda e volume, la partenza va in pausa e mostra «Riprendi qui»; «Annulla» per 10 s |
| 172 | [«Continua qui»: brani mancanti e suggerimento](fasi/fase-172-continua-qui-brani-mancanti-e-suggerimento.md) | I brani che l’arrivo non ha suonano dalla partenza via LAN con un gettone di 12 h; notifica «Condivido brani con …» sulla partenza; pillola «Continua qui» quando un altro dispositivo mio suona |
| 173 | [«Azioni complete»](fasi/fase-173-azioni-complete.md) | Playlist rinominate ed eliminate con «Annulla» per 10 s (anche le intelligenti), menu completo sui risultati online (Preferito, Vai all’album, Dettagli, Condividi), preferiti, playlist e condivisione sulle selezioni con brani in streaming |
| 174 | [Podcast](fasi/fase-174-podcast.md) | Menu completo e selezione multipla delle puntate, ricerca, filtri e ordine per feed, puntate nelle playlist «tenute» anche dopo la disiscrizione, colonna `link` (migrazione 26) e condivisione |
| 175 | [Offline automatico](fasi/fase-175-offline-automatico.md) | Preferiti, daylist, ascolti recenti e playlist segnate si scaricano da soli su rete non a consumo in un’area Offline con tetto (migrazione 27); suonano senza rete; un brano che esce dalle liste perde il file |
| 176 | [Ripresa all’aggancio](fasi/fase-176-ripresa-all-aggancio.md) | Solo Android: collegando un dispositivo Bluetooth scelto la coda riparte dal punto salvato; ad app chiusa la notifica «<nome> collegato» la riprende con un tocco; su Android 12+ «Riprendi da solo» con l’associazione di sistema; niente ripresa se suona già, in Jam o a coda vuota |
| 177 | [Controllo della libreria e versione migliore](fasi/fase-177-controllo-libreria-e-versione-migliore.md) | Pagina «Controllo della libreria» con i problemi contati e corretti in blocco; un brano di bassa qualità si sostituisce con una versione migliore tenendo playlist, ascolti e preferito, il vecchio file resta 30 giorni nel cestino dell’app con «Ripristina»; doppioni a 3 s |
| 178 | [Regole su dispositivo e «Un anno fa oggi»](fasi/fase-178-regole-su-dispositivo-e-un-anno-fa-oggi.md) | Playlist intelligenti con «scaricato-qui», «solo-streaming», «in-offline» e «su:<dispositivo>» da un inventario scambiato a ogni sync coi dispositivi miei (migrazione 28); riga «Un anno fa oggi» sulla Home |
| 179 | [Trasloco: abbinamento, dati e file](fasi/fase-179-trasloco-abbinamento-dati-e-file.md) | «Trasloco» fra due dispositivi miei: abbinamento col PIN e conferma sul vecchio, copia dei file con controllo dello spazio e sha256 (mai sovrascrivere), dati con i percorsi riscritti nel restore in attesa, «Sostituisci» o «Unisci»; il vecchio resta invariato |
| 180 | [Trasloco: ripresa, avanzamento e riepilogo](fasi/fase-180-trasloco-ripresa-avanzamento-e-riepilogo.md) | Il trasloco regge le interruzioni: giornale di ripresa che salta i file già verificati, servizio «Trasloco in corso» e Wi-Fi tenuto acceso su Android, avanzamento con tempo stimato e «Annulla» su entrambi i dispositivi, avviso lite, riepilogo con i file saltati e il motivo, testi in sei lingue |
| 181 | [Rete di sicurezza e misure di base](fasi/fase-181-rete-di-sicurezza-e-misure-di-base.md) | Refactor «audit-completo», W0: fixture di filo, DB, preferenze e backup della 1.9.0, caratterizzazione di audio, import, condivisione e UI, test JVM Android, cricchetto (strati, cicli, dimensioni, catch muti), misure di base in `refactor/audit-completo/misure.md`. Nessun codice di `lib/` cambiato. |
| 182 | [Funzioni tolte e chiavi ritirate](fasi/fase-182-funzioni-tolte-e-ritirate.md) | Via «Scarica i brani da Shazam», carta Exportify in Home con pagina dell'onboarding e promemoria, ricetta F-Droid; `shufflePlus` fuori dalla sincronizzazione; `kRetiredSettingKeys` potato a ogni avvio e a ogni ripristino; «aggiungi» decide da un punto solo secondo «Sul dispositivo». |
| 183 | [Controllo libreria](fasi/fase-183-controllo-libreria.md) | Una sola schermata «Controllo libreria» a sezioni al posto di Revisione, Brani mancanti, Duplicati e Salute: cercatore unico `LibraryCheckRepository`, «Non sono duplicati» rispettato anche nei conteggi, un solo ingresso (⋮ della Libreria), Memoria e Impostazioni aprono la sezione giusta. |
| 184 | [Dispositivi, Cassa e collegamento manuale](fasi/fase-184-dispositivi-e-collegamento-manuale.md) | Il foglio Dispositivi è l'unico punto per invio, «Continua qui», Jam, Sincronizza e Trasloco; «Condivisione» diventa «Collegamento manuale»; la cassa è una sezione delle uscite della Jam; dispositivi omonimi distinti e «Rimuovi i vecchi». Prova a due telefoni rimandata (Redmi occupato). |
| 185 | [Un solo «Offline» e un solo «Usa i dati mobili»](fasi/fase-185-offline-e-dati-mobili.md) | «Usa i dati mobili» con le eccezioni per funzione al posto di quattro interruttori (migrati senza cambiare cosa usa i dati); playlist, playlist intelligenti e album con un solo «Offline» («Per sempre» / «Gestiti da soli»); nessun brano tenuto due volte. |
| 186 | [Impostazioni: ordine, Aspetto sul computer, Backup](fasi/fase-186-impostazioni-ordine-aspetto-e-backup.md) | Indice a quattro gruppi, download e Daylist dentro «Online», Statistiche e una riga «Svuota» per cache in Memoria, testo e sfocatura anche sul computer, tema «Sistema», backup automatico nella pagina Backup. |
| 187 | [Funzioni nuove: piattaforma, coda e ricerca](fasi/fase-187-funzioni-nuove-piattaforma-coda-e-ricerca.md) | Podcast aggiornati in background, notifiche sul computer (Linux D-Bus, Windows `windows_notification`), Podcast/Daylist/Offline in Android Auto, «Apri con» su Android e nell'installer Windows, «Svuota» della coda con «Annulla», risultati della libreria mentre si scrive. |
| 188 | [Schema v29: indici, cartelle nascoste, guardia](fasi/fase-188-schema-v29.md) | Indici FK, «Rimuovi cartella» che nasconde (`hidden_by_folder`) con riadozione delle cartelle annidate, `plays.context_uuid` per «Riprendi», `onUpgrade` in transazione, rifiuto di un DB più nuovo con ripristino da backup. |
| 189 | [Dati dell'utente legati al brano: dalle preferenze al database](fasi/fase-189-dati-per-brano-nel-database.md) | Romanizzazioni, testi a mano e «Da rivedere»/«Non sono duplicati» passano dalle preferenze a due tabelle con chiave esterna, che seguono le righe in fusioni, download e cancellazioni; doppia scrittura in questa versione. |
| 190 | [Chiavi delle impostazioni e `KeyValueStore`](fasi/fase-190-chiavi-delle-impostazioni-e-keyvaluestore.md) | Una sola fonte per i nomi delle chiavi (`PrefKeys`) e per le loro classi, interfaccia `KeyValueStore` al posto delle `SharedPreferences` sparse, scrittura solo delle chiavi cambiate, modi come enum; nessun formato salvato cambia. |
| 191 | [File delle impostazioni sul computer e ripresa della sessione](fasi/fase-191-file-impostazioni-desktop-e-ripresa.md) | Su Linux e Windows le impostazioni stanno in `settings.json` scritto in modo atomico con copia di riserva e migrazione al primo avvio; la sessione di riproduzione sta in una chiave sola e una coda senza id non sovrascrive l'ultima reale. |
| 192 | [Scrittura dei tag sicura (Android) e lettura che conserva i dati](fasi/fase-192-scrittura-dei-tag-sicura.md) | Su Android la scrittura dei tag non tronca più il file dell'utente: copia dell'originale, giornale, installazione MediaStore con verifica sha256 e ripristino in caso di errore; una lettura fallita non sovrascrive una riga buona. |
| 193 | [Backup, ripristino e trasloco senza residui né perdite](fasi/fase-193-backup-ripristino-e-trasloco.md) | Backup di sistema limitato a database e impostazioni, telefono ripristinato senza clonare `deviceId` e dispositivi fidati, `applyPendingRestore` che non perde lo staging, restore a flusso e trasloco senza residui né file duplicati. |
| 194 | [Errori visibili e gestore globale](fasi/fase-194-errori-visibili-e-gestore-globale.md) | Ogni errore non catturato va in `codecore.log` tramite il gestore globale; le azioni che annunciavano un successo falso (Scarica, import, Jam, Continua, Android Auto, online) dicono la verità, e le impostazioni non salvate avvisano. |
| 195 | [Dipendenze entro i vincoli attuali](fasi/fase-195-dipendenze-nei-vincoli.md) | `pub upgrade` nei vincoli (Riverpod 3.5, drift 2.35.4, sqlite3 3.9, archive 4.7, file_picker 13.5), via `cupertino_icons`, ML Kit 1.0.3, avvisi di licenza delle native incluse nelle Licenze, `scripts/check_forks.sh` con `MODIFICHE.md` e job settimanale «fork da riallineare». |
| 196 | [`basic_utils` sostituito da `pointycastle`](fasi/fase-196-basic-utils-a-pointycastle.md) | Codec DER/PEM, certificato autofirmato ed ECDSA nostri su `pointycastle`, byte per byte uguali alla 1.9.0 sui fixture; chiavi e firme dei peer validate; abbinamento, invio e Continua provati fra un telefono nuovo e uno con la 1.9.0. |
| 197 | [Flutter 3.50 e pacchetti sbloccati](fasi/fase-197-flutter-3-50-e-pacchetti-sbloccati.md) | Flutter 3.50.2 / Dart 3.14, import Material da `material_ui`, window_manager 0.7 / tray_manager 0.9 / nativeapi 0.6, sodium 4.1.5, xml 7.2, AGP 9.1.1; anello di avanzamento di nuovo accessibile con TalkBack; misure contro la 3.47 dello stesso giorno (raster della Libreria da rivedere); `desktop_drop` resta 0.8. |
| 198 | [Aiuti condivisi di rete e file](fasi/fase-198-aiuti-condivisi-rete-e-file.md) | `lib/services/net/` (newDio/cloneDio, RetryPolicy, WebClient, budget, risposte a intervalli) e `lib/core/files/` (PartFile con nome prenotato in memoria, sha256, writeAtomic ovunque); ricezione LAN con un `.part` per lavoro e tetto alla dimensione dichiarata e a 2 GiB. |
| 199 | [Aiuti condivisi: dati, testo e tipi](fasi/fase-199-aiuti-condivisi-dati-testo-e-tipi.md) | `chunked`/`inChunks` per le liste IN (17 copie di `i += 500` e i `isIn(` non divisi), N+1 della salute della libreria e di `tracksOfAlbums`, SQL della copertina automatica unico, una sola chiave «stessa canzone» (`songKey`), un solo parser di `TrackRef`, `enum TrackKind` al posto dei 28 literal, costruttori che rispettano le invarianti nei tipi di risultato Jam/Continua. Formati salvati e di filo invariati. |
| 200 | [Strati: nessuna importazione nel verso sbagliato](fasi/fase-200-strati-e-importazioni-vietate.md) | `data/` non importa più da `services/` (29 import da 13 cartelle), i servizi e i provider non importano `ui/` (F-110, F-207), i tipi di valore scendono allo strato più basso che li usa (`core/<area>/`), i tipi di `youtube_service` stanno in `core/online/yt_types.dart`. Solo spostamenti con `export` temporaneo, un gruppo per commit; il cricchetto perde le eccezioni corrispondenti. |
| 201 | [Cicli fra servizi e divisione di `online/`](fasi/fase-201-cicli-fra-servizi-e-divisione-di-online.md) | Zero cicli fra le cartelle di `services/` (sei oggi: audio↔online, import↔online, karaoke_video↔online, online↔recognition, online↔share, online↔stream) e `online/` (89 file, 14,9k righe) divisa in `catalog/`, `ytdlp/`, `enrich/`, `search/`; `lrc_parser` e `lyrics_translator*` in `services/lyrics/`, `media_publisher` in `services/files/`. Solo spostamenti. |
| 202 | [`CodecoreAudioHandler`: estrazioni 1-5](fasi/fase-202-audio-handler-estrazioni-1-5.md) | Il handler da 2475 righe cede le sue responsabilità più isolate a collaboratori con porte esplicite, un'estrazione per commit con la sequenza `playbackState`/`mediaItem` identica: `ListenTracker`, `EpisodeBookmarks`, `RadioSession`, `KaraokeLink`, `PlayableFinder` (con un solo predicato a lotti e `PlayQueue.items` non copiato). Le correzioni di bug stanno in commit separati. Restano fuori: passi 6-10 (fase 203). |
| 203 | [`CodecoreAudioHandler`: estrazioni 6-10 e `QueueId`](fasi/fase-203-audio-handler-estrazioni-6-10-e-queueid.md) | Completare lo spezzamento: `MediaSessionPublisher`, `RemoteLink`, `TrackLoader` + `LoadFailurePolicy` (il passo più rischioso: ultimo, coi test d'insieme), `ResumeRestorer` (con il protocollo oggi diviso con `playback_persistence.dart`), poi `QueueId`/`TrackId` come extension type (nessun cambio di formato: restano `int`). |
| 204 | [`PlaylistImportService` a collaboratori](fasi/fase-204-import-di-playlist-a-collaboratori.md) | `PlaylistImportService` (1315 righe, con `SharedPreferences` dentro) diventa una facciata con `ImportFlagsStore`, `ImportMatching`, `ImportDownloads`, `ImportRunner`; via il flag `streaming` sempre vero e il ramo morto; `_process` (114 righe) a passi. API pubblica invariata. |
| 205 | [Protocollo Jam a file piccoli e `JamMessage` tipizzato](fasi/fase-205-protocollo-jam-tipizzato.md) | `jam_protocol.dart` (1090 righe) si divide in canale, handshake, codici, schema e messaggio (resta come barile di `export`); `JamMessage` diventa una `sealed class` con una sottoclasse per `JamMsg`, costruita nello schema (parse, non validate) con byte sul filo identici (fixture 1.9.0). Guest e ponte leggono campi tipizzati. Router con un metodo gestore per rotta. |
| 206 | [`share_hub` a collaboratori e HTTPS per la modalità PIN](fasi/fase-206-share-hub-e-https-per-il-pin.md) | `ShareHubNotifier` (1170 righe) tiene solo stato: `HubServer`, `HubOffers` (`accept` a passi nominati), `HubPairing`, sweep dei lease accanto a `ContinueLeases`. Poi la modalità PIN passa su HTTPS con l'identità TLS dell'app, HTTP resta per i dispositivi con la 1.9.0; le mappe di `LanGuard` si potano. Router da 214-221 righe a un metodo per rotta. |
| 207 | [Provider: player, shuffle, Jam e stato](fasi/fase-207-provider-del-player-e-stato.md) | Chiudere il ciclo `player_providers ↔ shuffle_plus_providers` e portare sotto 600 righe i provider giganti (`player_providers`, `jam_providers`, `continue_providers`, `move_providers`, `shuffle_plus_providers`): modelli e porte separati dai controller, `PlayFromSearch` e `SimilarSession` estratti, repository costruiti nel grafo dei provider, unioni etichettate come `sealed` (`LibraryEntry`, `ActivityRef`), stati fase-più-nullable con costruttori per fase. |
| 208 | [`SettingsStore`, `TrackRepository` e repository grandi](fasi/fase-208-settings-store-e-repository-dei-brani.md) | `SettingsStore` (1232 righe) diventa una facciata con codec per dominio e `PlaybackSessionStore`; `TrackRepository` (1552) si divide in letture/scansione, righe stream, testi, copertine, scritture; `podcast_repository`, `playlist_sync_repository`, `user_data.dart`, `tables.dart` sotto 600. Chiamanti invariati (facciata); poi provider dedicati e migrazione meccanica dei chiamanti. |
| 209 | [Interfaccia: file e `build` grandi (1)](fasi/fase-209-interfaccia-file-grandi-1.md) | Portare sotto le soglie (file ≤ 600, `build` ≤ 150) i file di interfaccia più grandi: `library_screen`, `playlist_detail_screen`, `daylist_settings`, `track_actions`, `track_row`, `settings_pages`, con un widget per commit e `ref.watch(select)` al posto dell'intero `settingsProvider`. Goldens confrontati, non rigenerati. Nessun cambio visivo (i cambi dei mockup sono nelle fasi 219-224). |
| 210 | [Interfaccia: file e `build` grandi (2)](fasi/fase-210-interfaccia-file-grandi-2.md) | Finire il lavoro della 209 sui rimanenti file UI sopra soglia: Now Playing (`now_playing_cards`, `now_playing_screen`, `queue_sheet`), `podcast_detail_screen`, `online_results`, `onboarding_pages`, `jam_player`, `playlist_sheet` e ogni `build` > 150 righe rimasto; il cricchetto a fine fase ha lista di eccezioni **vuota** per la UI. Il restyling di Now Playing è della fase 221 (qui solo struttura). |
| 211 | [Servizi grandi rimasti e fine del cricchetto](fasi/fase-211-servizi-grandi-rimasti-e-fine-del-cricchetto.md) | Ultimi file sopra 600 righe nei servizi (`musicbrainz_client`, `smart_search`, `track_recognizer`, `stream_preparer`, `shuffle_plus_controller`, `separation_service`) con Extract Function sui metodi > 60 righe (`_run`, `_gather` 232, `_fill` 125), parser di risposta separati dai client; catena delle miniature, corsa su «elimina modelli» e fine del cricchetto: eccezioni = 0 in tutto `lib/`. |
| 212 | [Robustezza di «Continua qui», Jam e collegamento MQTT](fasi/fase-212-robustezza-di-continua-jam-e-rete-locale.md) | Correggere i difetti piccoli ma reali dei servizi di passaggio fra dispositivi, ora che i file sono spezzati: il timeout di 20 s di «Continua qui» deve fermare davvero il passaggio, un `/release` perso non lascia vivo il lease, la tabella dei lease e `revoke*` si comportano, `JamBridge` raggiunge `unreachable` dopo una perdita di connessione, `MqttClientLink` non lancia NPE né uccide il socket con due `connect()` e chiude i suoi controller con un tetto sul payload. |
| 213 | [Robustezza di download, cache dello streaming, podcast e radio](fasi/fase-213-robustezza-di-download-cache-e-podcast.md) | Rendere affidabili i servizi di rete a lungo corso: |
| 214 | [Avvio a freddo più veloce](fasi/fase-214-avvio-a-freddo-piu-veloce.md) | Il primo frame arriva molto prima: gli ~17 `await` sequenziali prima di `runApp` (restore pendente, cartella copertine, `AudioService.init`, `SettingsStore.open`, migrazione D-665, ponte widget, nome/modello dispositivo, posizione, cache streaming, finestra, tray) passano in parallelo o dopo il primo frame, con splash al posto della finestra nera. |
| 215 | [Piattaforme: Android e computer](fasi/fase-215-piattaforme-android-e-computer.md) | Android: cleartext solo per rete locale, Wi-Fi lock con timeout, `!!` tolti dai canali, permessi e `requestLegacyExternalStorage` motivati, canali con un solo tipo d'errore, audio focus/ducking provati. Computer: sospensione/ripresa e cambio dispositivo audio, tray che si rivaluta, licenza GPLv3 nel metainfo Flatpak. |
| 216 | [Aggiornamenti desktop firmati Ed25519](fasi/fase-216-aggiornamenti-desktop-firmati.md) | Gli aggiornamenti Windows e AppImage si firmano con una chiave Ed25519: la privata nei segreti GitHub (la crea l'utente), la pubblica nell'app, la verifica con `sodium` (già presente); un file senza firma valida non si installa. |
| 217 | [CI: permessi minimi, azioni fissate, durata](fasi/fase-217-ci-sicurezza-e-durata.md) | Workflow con permessi minimi (`permissions: contents: read`; `write` solo nel job `publish`), azioni di terzi pinnate per SHA con Dependabot, notturno che può diventare rosso, versione dell'app e di Flutter in un solo posto, `scripts/*` non più contati come «solo documenti», cache Gradle/Cargo nel rilascio, Windows in parallelo a Linux, su master solo build (la suite è già passata nella PR), integrazione Linux promossa a controllo richiesto dopo la finestra di verde, `__pycache__` fuori dall'albero. |
| 218 | [Test veloci e affidabili](fasi/fase-218-test-veloci-e-affidabili.md) | La suite completa scende dai ~18-25 min attuali: i `Future.delayed` reali diventano `fakeAsync` (604 in 91+ file, si parte dai 10 peggiori), i test instabili si correggono o si etichettano con un tag, il test saltato da 3 minuti gira in millisecondi, i test di caratterizzazione della vecchia UI vengono tolti quando il comportamento è sostituito, filesystem/tempo/rete reali isolati e misurati, i punti a rischio con test debole o assente ricevono il loro. |
| 219 | [Percorsi: Libreria, Home e playlist](fasi/fase-219-percorsi-libreria-home-e-playlist.md) | Meno tocchi e meno vicoli ciechi nei percorsi 1, 3, 4, 6 (suonare dalla libreria, aggiungere a playlist, creare una playlist, casuale su tutto): testata e filtri della Libreria che si ritirano allo scorrimento, griglia senza colonna vuota, conteggi coerenti con la nota «esclusi N nascosti», un solo gruppo «Riproduci / Casuale», Home con «Riprendi» visibile, nome playlist mai vuoto, foglio di creazione senza elenco playlist, ultima playlist come prima riga. |
| 220 | [Percorsi: dettagli del brano, risultati online e podcast](fasi/fase-220-percorsi-brano-online-e-podcast.md) | Un solo foglio «Dettagli» del brano (sceglie i campi per tipo di riga; la Jam lo riusa), foglio azioni da 16 voci riordinato, righe dei risultati online meno affollate, pagina Podcast con errore vero e contesto, artisti seguiti «Da confermare» spiegati, Registro «Da confermare» leggibile oltre al barrato, Radio con le radio salvate in vista, foglio d'import Exportify meno denso. |
| 221 | [Now Playing](fasi/fase-221-now-playing.md) | Il player come nel mockup approvato: barra di stato leggibile sul tema chiaro dopo la visita al player, copertina più piccola così la scheda «Testo» si intravede in fondo al primo schermo (tocco o scorrimento la apre), un solo indicatore di avanzamento con contrasto sufficiente e un nodo semantico che non copre la copertina, pulsante Ripeti che annuncia lo stato. Variante desktop (~1000 px). |
| 222 | [Accessibilità e colori](fasi/fase-222-accessibilita-e-colori.md) | Contrasto ≥ 4,5:1 nelle coppie di token che non lo raggiungono (testo) e ≥ 3:1 per i componenti, bersagli di tocco ≥ 48 dp, campi di testo con nome per le tecnologie assistive, slider che espongono il valore (non la percentuale normalizzata), colore delle azioni pericolose distinto dall'accento anche quando l'accento è rosso. Un test automatico per ogni famiglia. |
| 223 | [Disegno: token, dialoghi e difetti di schermata](fasi/fase-223-disegno-token-dialoghi-e-difetti-di-schermata.md) | Spaziature e raggi dai token (`CcDims`, 388 literal), durate da `CcMotion`/`CcTiming`, dialoghi e caricamenti dai mattoni condivisi; difetti di schermata singoli: equalizzatore sotto il dock, liste spoglie («Brani non trovati», «Da revisionare»), ricerche recenti, editor della playlist intelligente, stati vuoti, form «Modifica info», editor dei temi, anello Memoria, widget Android ridimensionabili, pagine informative. |
| 224 | [Velocità dell'interfaccia](fasi/fase-224-velocita-dell-interfaccia.md) | Meno memoria e meno lavoro inutile: tetto della `imageCache` anche sul desktop, decodifica con `cacheWidth/Height`, liste di revisione e piano d'import con costruzione pigra, nessun `setState` d'intero widget su timer da 1-3 s, un solo `BackdropFilter` che rispetta l'impostazione, Home che va a riposo, stalli nello scorrimento della griglia, provider family che si eliminano, `watch(settingsProvider)` con `select`. |
| 225 | [Testi: nativi in sei lingue, chiavi morte, stringhe fisse](fasi/fase-225-testi-nativi-chiavi-morte-e-stringhe-fisse.md) | Tutto ciò che l'utente legge è nelle sei lingue: azioni della notifica multimediale, nomi dei canali di notifica Android, stringhe di widget e tile (fr/pt mancanti), nome del tile; le 51 chiavi ARB morte sono tolte; i 4 testi fissi in Dart passano da ARB; traduzioni identiche all'italiano controllate; parole inglesi nelle stringhe italiane corrette. |
| 226 | [Glossario, tono e apostrofi](fasi/fase-226-glossario-tono-e-apostrofi.md) | Una parola per concetto in tutte e sei le lingue come da glossario approvato: |
| 227 | [Documenti: aree, inventario, registro e indice](fasi/fase-227-documenti-d-area-inventario-e-registro.md) | Documenti allineati al codice finale: `libreria-e-dati.md` a schema v29, `features.md` con le righe unite/nuove, `decisioni.md` con i «Superata da» e l'indice per area, `prossimi-lavori.md` senza registro, fasi 147/148 nello storico, README senza affermazioni stantie, `00-INDICE.md` con le cartelle oggi non indicizzate, una sola fonte per ogni fatto. Il glossario sta solo in `ui-e-design.md`. |
| 228 | [Istruzioni agli agenti e regole di lavoro](fasi/fase-228-istruzioni-agli-agenti-e-regole-di-lavoro.md) | `CLAUDE.md` accorciato (~49 → ~30 righe, secondo `writing-for-agents`: puntatori con condizione, una sola fonte, frasi positive); `docs/01-regole-di-lavoro.md` senza rimandi a file che non esistono e con le regole vere (600/150, server in ascolto, rete, pacchetti, parallelismo di `/pilot`); `.claude/obiettivo.md` diventa `.claude/pilot.md` potato (65 → ~30 righe) e `/obiettivo` sostituito da `/pilot` ovunque. |
| 229 | [Chiusura: misure finali, analisi chiusa, handoff](fasi/fase-229-chiusura-misure-finali-e-handoff.md) | Confrontare le misure finali con la baseline di `misure.md` (stessi comandi), chiudere `analisi.md` con ogni F-ID e la sua fase, verificare la copertura, aggiornare `handoff.md`, portare i documenti del refactor nello storico. Nessun codice di prodotto cambia (salvo correzioni emerse dalle misure). |
| 230 | [Rete di sicurezza](fasi/fase-230-rete-di-sicurezza.md) | Test di caratterizzazione verdi su master per Riprendi, Statistiche, Daylist, playlist intelligenti, Memoria, artisti uniti e cronologia di ricerca, equalizzatore; base delle guardie (D-873) e criteri comuni di fine fase scritti nelle fasi 231-238. Nessun codice di `lib/` cambia. |
| 231 | [Daylist più varia e «Salva come playlist»](fasi/fase-231-daylist-piu-varia.md) | Brani propri estratti a caso con peso dagli ascolti, penalità su quelli delle ultime 5 daylist, ~15% di riscoperte, semi della radio fra i primi 20 (brani in comune fra daylist di fila: al massimo 6%, 22% con soli 90 brani in libreria e nessun suggerito; soglia 30%); «Salva come playlist» nel menu ⋮. |
| 232 | [Esclusione dalle statistiche](fasi/fase-232-esclusione-dalle-statistiche.md) | Schema v30 (`exclude_from_stats` con data), voce nel menu del brano, elenco «Esclusi dalle statistiche» con «Riammetti»; vince la modifica più recente in backup e sincronizzazione (D-1077); PR #370 |
| 233 | [Highlights](fasi/fase-233-highlights.md) | Mese in evidenza con barre giornaliere e scarto, classifica numerata con ascolti, artisti in fila, impaginazione desktop a 12 colonne; nessun cambio di dati |
| 234 | [Riprendi a ruota](fasi/fase-234-riprendi-a-ruota.md) | Tessere tonde con anello spezzato (`BrokenRingPainter` pubblico), ruota scritta a mano (trascinamento orizzontale con inerzia, frecce, tasti, tocco, azioni Semantics), titolo grande sotto, il centro gira solo per la coda e con `spinCover`; elenco completo accanto o sotto su desktop (D-1078) |
| 235 | [Memoria](fasi/fase-235-memoria.md) | Slot finale fisso nelle righe (cartelle con la sola icona «Apri», «Svuota» compatto), una sola voce «Controllo libreria» al posto di «Duplicati» e «Brani non trovati», elenco dei brani per formato con ricerca, selezione e riproduzione (D-1052) |
| 236 | [Artisti uniti, ricerca, anteprima](fasi/fase-236-artisti-ricerca-anteprima.md) | Artisti uniti con immagine, numero di profili, data e «Già seguito» (mai l'id `UC…`); cronologia propria della ricerca in Libreria (10 voci rimovibili, salvate con Invio o con un risultato); anteprima dei primi 30 brani nell'editor delle playlist intelligenti con le schede soddisfatte |
| 237 | [Equalizzatore e Shazam](fasi/fase-237-equalizzatore-e-shazam.md) | Dieci preset per genere (curve interpolate sulle bande del dispositivo) in una riga di chip che scorre; sul computer la schermata dice che l'equalizzatore non c'è; nota nell'intestazione di «Da Shazam» |
| 238 | [Playlist YTM nella ricerca](fasi/fase-238-playlist-ytm-nella-ricerca.md) | Riga «Playlist» (playlist di utenti YouTube Music) nella ricerca online, solo flavor full; filtro InnerTube verificato dal vivo il 2026-12-18 (diverso da quello di ytmusicapi); budget 3 richieste |
| 239 | [Chiusura giro-dicembre](fasi/fase-239-chiusura.md) | Misure finali e «Esito» di ogni F-1501..F-1523 in `refactor/giro-dicembre/analisi.md`, `features.md` con 9 righe FE nuove (FE-282..FE-290), documenti d'area e registro (D-725 e D-433 annotate come modificate), refactor e mockup spostati nello storico; correzione del plurale francese e portoghese di `summaryLibrary` |
| 240 | [Taglio: riproduzione](fasi/fase-240-taglio-riproduzione.md) | Schema v31 (inizio e fine del taglio), ClippingAudioSource solo sui brani tagliati, dissolvenza 0,5 s, durata tagliata in righe, somme e regole, «Ascolta intero» una volta, campi nel «Modifica brano», regola del file sostituito |
| 241 | [Taglio: editor](fasi/fase-241-taglio-editor.md) | Foglio «Taglia inizio/fine» con maniglie accessibili (tastiera, TalkBack ±1 s), anteprima di 5 s su un lettore separato, «Apri editor» dal «Modifica brano», «Salta inizio/fine…» e «Togli taglio» in blocco |
| 242 | [Taglio: backup, sync, Jam](fasi/fase-242-taglio-backup-sync-jam.md) | Il taglio entra nel backup (rimozione datata), nella sync tra dispositivi (vince il più recente, controllo d'altro file e ricontrollo all'applicazione, anteprima con i tagli) e nella Jam (campi opzionali, lettura tollerante); esclusi i tagli dei brani in streaming dalla sync e quelli degli ospiti remoti nella Jam |
| 243 | [Rete di test e misure «prima»](fasi/fase-243-rete-e-misure.md) | Test che fissano il comportamento di oggi nelle aree di giro-natale (link, Jam 1.9.0, sync, player, riprendi), `perf_background.py` per le misure in sfondo e base di misura sul Redmi con `master` `afb3a046` |
| 244 | [Link condivisi](fasi/fase-244-link-condivisi.md) | Playlist e brano ascoltabili da un link FK3 (titolo, artista, durata), pagine nell'app e sul web, «Ho già l'app: aprila», incolla nella ricerca |
| 245 | [File .m3u8](fasi/fase-245-file-m3u8.md) | File .m3u8 arricchito (formato `#FK-META`), aperto e importato con un tocco su Android e computer, «Importa» scrive solo nei campi vuoti |
| 246 | [Metadati](fasi/fase-246-metadati.md) | Crediti sincronizzati, traduzioni salvate, copertine dei brani in streaming salvati |
| 247 | [«Riprendi» e consumo](fasi/fase-247-riprendi-e-consumo.md) | Anello vivo di «Riprendi», meno lavoro in background a schermo spento, arricchimento in pausa da solo |
| 248 | [Player: pannelli](fasi/fase-248-player-pannelli.md) | Bordo del testo di 26 dp, foglio con quattro pannelli (testo, curiosità, crediti, coda), a destra sul computer |
| 249 | [Barre di frequenza](fasi/fase-249-barre.md) | Barre «Corona» attorno alla copertina da un'analisi salvata in cache, interruttore «Barre» spento di serie |
| 250 | [Jam: un solo player](fasi/fase-250-jam-player.md) | La Jam usa il player normale con una sorgente propria; persone, «Invita», riga delle uscite, quattro pannelli, stati vuoti con azioni |
| 251 | [Jam: comandi del player](fasi/fase-251-jam-comandi.md) | Casuale e ripeti condivisi, cuore, ascolti in cronologia, equalizzatore, timer e traduzione sul proprio dispositivo; nascosti con un host vecchio |
| 252 | [Jam: richieste d'ingresso](fasi/fase-252-jam-richieste.md) | Più richieste in elenco con una sola notifica, amici per primi, «aspetta» invece di «occupato», ingresso con il codice di nuovo funzionante |
| 253 | [Sfondi a colori ed editor del tema](fasi/fase-253-sfondi.md) | Quattro tipi nuovi di sfondo in due stili, leggibilità garantita, animazione spenta di serie, sfondo del tema nel player, editor con tavolozze |
| 254 | [Caselle di testo e Memoria](fasi/fase-254-caselle-memoria.md) | Un solo riquadro per le caselle di testo, pillola solo per le ricerche, righe di Memoria con la dimensione sul bordo destro |
| 255 | [Statistiche e foto degli artisti](fasi/fase-255-statistiche.md) | Pagina «Il podio», foto degli artisti da YouTube Music tenute sul dispositivo, classifiche che si toccano, stessi componenti in Home |
| 256 | [Impostazioni: registro, pagine e «Schede»](fasi/fase-256-impostazioni-pagine.md) | Impostazioni nella barra in basso con Memoria e Registro dentro, pagine corte con «Altre opzioni», nomi comprensibili, una sola scelta per i download; tolta dai recenti l'app si ferma, tranne in Jam |
| 257 | [Impostazioni: ricerca e salto alla voce](fasi/fase-257-impostazioni-ricerca.md) | Campo di ricerca nelle Impostazioni con sinonimi in 6 lingue: il tocco apre la pagina, scorre alla voce e la illumina |
| 258 | [Chiusura giro-natale](fasi/fase-258-chiusura.md) | Misure finali sul Redmi (nessun peggioramento sulla 1.9.2 misurata lo stesso giorno), «Esito» di F-1524..F-1664, FE-296..FE-320, documenti d'area, versione 1.10.0; piano e mockup nello storico |
| 259 | [Rete di test e misure «prima» (libreria-e-ricerca)](fasi/fase-259-sicurezza-e-misure.md) | Prove su dati, backup, sincronizzazione, ordini e pagine di oggi prima di cambiarli; tabella delle misure «prima», Cronologia compresa |
| 260 | [Etichette via del tutto (schema 32)](fasi/fase-260-etichette-via.md) | Le Etichette spariscono da schermate, ricerca, regole, sincronizzazione e backup; schema 32 senza `user_tags` e `track_tags`; i backup vecchi si aprono ancora |
| 261 | [«Ordina per»: un tipo, un foglio, una scelta per schermata](fasi/fase-261-ordina-per.md) | Un solo foglio «Ordina per»: ogni elenco ricorda il suo ordine, sincronizzato come una riga; criterio e verso a parole; ordini calcolati in SQL nei due versi |
| 262 | [Pezzi comuni: titoli, righe, filtri, ricerca, larghezze, errori](fasi/fase-262-pezzi-comuni.md) | Pezzi comuni: titolo di pagina 24, copertine 48, filtri rettangolari con spunta, campo di ricerca sotto il titolo, larghezze 1136 e 960; errori del database mostrati entro 2 secondi |
| 263 | [Libreria: solo pulsanti, con Album, Playlist e Artisti](fasi/fase-263-libreria-pulsanti.md) | La Libreria è una pagina di pulsanti; Playlist, Album e Artisti hanno la loro schermata con ricerca, filtri e «Ordina per»; la lente cerca in tutto ciò che è salvato |
| 264 | [Schermate della Libreria: ricerca e «Ordina per» ovunque](fasi/fase-264-schermate-libreria.md) | Ricerca e «Ordina per» in ogni schermata della Libreria, suggeriti di un genere solo con Casuale+ |
| 265 | [Cerca in tre sezioni: Musica, Podcast, Radio](fasi/fase-265-cerca-tre-sezioni.md) | Cerca in tre sezioni (Musica, Podcast, Radio), Top 100 con scelta del paese, artisti più ascoltati |
| 266 | [Podcast: scoperta in Cerca, salvati in Libreria](fasi/fase-266-podcast.md) | Podcast: classifica del mondo e categorie in Cerca, seguiti ed episodi con il cuore in Libreria |
| 267 | [Radio: scoperta in Cerca, salvate in Libreria](fasi/fase-267-radio.md) | Radio: vicino a me, più ascoltate e generi in Cerca, solo le salvate in Libreria |
| 268 | [Cronologia: calendario, ricerca, togliere un ascolto](fasi/fase-268-cronologia.md) | Cronologia: calendario, ricerca e rimozione di un ascolto, solo su questo dispositivo |
| 269 | [Registro](fasi/fase-269-registro.md) | Il Registro si apre su ciò che va guardato, con la causa dei download falliti e «Riprova» |
| 270 | [Coerenza e nomi](fasi/fase-270-coerenza-e-nomi.md) | Gli stessi segni ovunque, anello e raggi nuovi, tessere dei generi con un disegno, nomi uguali in sei lingue |
| 271 | [Chiusura libreria-e-ricerca](fasi/fase-271-chiusura.md) | Misure finali sul Redmi, «Esito» di F-1665..F-1874, funzioni, documenti e decisioni allineati, versione 1.11.0 (schema 32); piano e mockup nello storico |
| 272 | [Player di radio ed episodi](fasi/fase-272-player-radio-podcast.md) | Player nuovi per radio (brano in onda, appena passati, riconnessione) ed episodi (capitoli, salti, descrizione) |
| 273 | [Generi in due livelli](fasi/fase-273-generi-due-livelli.md) | Pochi generi grandi con gli stili dentro, nomi uniti da una tabella, MusicBrainz e chiave Discogs facoltativa, rinomina, unione e correzione a mano; schema 33 |
| 274 | [Artisti separati, Daylist, intestazioni](fasi/fase-274-artisti-daylist-intestazioni.md) | Un brano di più artisti conta per ciascuno; Daylist con generi e stili calcolati; ciò che scorre si ferma sotto calendario e barre di ricerca |
| 275 | [«Riprendi», «Nuove uscite», playlist](fasi/fase-275-riprendi-uscite-playlist.md) | «Riprendi» a carosello con titoli, «Nuove uscite» in primo piano, importa a pagina ed esporta a foglio |
| 276 | [Album, artista e raccolte](fasi/fase-276-raccolte-album-artista.md) | Una testata sola con la copertina grande, il segno sulla copertina di ogni brano, artista uguale in locale e online con «Segui», «Tutti i brani» dell'artista |
| 277 | [Daylist come le altre raccolte](fasi/fase-277-daylist.md) | Testata e righe comuni con la durata totale; caricamento, errore, fascia spenta e pochi brani distinti; ora del cambio mai tagliata; umori modificabili con TalkBack |
| 278 | [Importazione e pulizia](fasi/fase-278-importazione-pulizia.md) | Ogni schermata dice lo stato e una sola azione: «Sistema N», una scheda per brano da scegliere, dubbi in cima, «Seleziona tutte» da Spotify; «Ripristina» con «Annulla», doppioni affiancati; un doppione ripristinato non perde più il file |
| 279 | [Dispositivi, condivisione, fogli della Jam](fasi/fase-279-dispositivi-condivisione.md) | Una scheda per dispositivo con stato e azioni; la sincronizzazione dice quali brani e playlist toglie, in ogni pulsante; «Collega a mano» in due compiti; volume e ritardo audio della Jam con un nome |
| 280 | [Controllo finale e chiusura del refactor](fasi/fase-280-chiusura-album-dispositivi.md) | 17 schermate controllate per tocco, etichette, contrasto e testo al 200 %, scuro e chiaro; corretti i difetti trovati provando l'app: associazione che chiudeva l'app, copie uguali richieste all'infinito, importazione in attesa senza via d'uscita |
| 281 | [Misura di ritmo e intensità, voce e lingua](fasi/fase-281-misura-ritmo-intensita.md) | BPM e intensità misurati dai file in carica o con «Misura ora», voce e lingua dai testi, quattro righe nei dettagli del brano; tabella `track_traits`, schema 34; provata sul Redmi |
| 282 | [Daylist: filtri al posto degli umori](fasi/fase-282-daylist-filtri.md) | Umori tolti; per fascia ritmo, intensità, epoca, voce e lingua con il numero di brani adatti sempre in vista e il loro elenco; estrazione a caso con generi in parti uguali e al massimo 2 brani per artista |
| 283 | [Correzioni a mano, playlist intelligenti, backup e sincronizzazione](fasi/fase-283-correzioni-regole-copie.md) | Ritmo, intensità, voce e lingua si correggono a mano, anche su più brani; la correzione segue il brano, sta nel backup e passa ai propri dispositivi; nuove regole nelle playlist intelligenti |
