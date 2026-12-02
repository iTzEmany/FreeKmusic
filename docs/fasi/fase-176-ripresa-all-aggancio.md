# Fase 176 — Ripresa all'aggancio

## Obiettivo
Solo Android: collegando un dispositivo Bluetooth audio scelto, l'ultima coda riparte dal punto in cui era; con l'app chiusa arriva sempre la notifica «<nome> collegato · Riprendi» e, dove Android lo permette
(associazione di sistema), la coda riparte da sola. Allo stacco di qualsiasi cuffia la musica va in pausa (si verifica prima se c'è già). Restano fuori: ripresa su desktop, una playlist diversa per dispositivo. Idea I-11.

## Riferimenti
Requisiti R-339…R-343 e R-344 (testi di questa fase) in `../feature/feature-offline-e-ripresa.md`. Decisioni del kickoff del 30/11: D-791 (Ripresa all'aggancio (I-11)), D-792 (Offline e ripresa ad app chiusa, sostituita su questo punto da D-802 (Architettura dei pacchetti A-E): la notifica «Riprendi» arriva sempre, l'associazione è un extra),
D-798 (Dettagli del pacchetto Offline e ripresa). Architettura: `../architettura/riproduzione-e-coda.md` § «Offline e ripresa (I-10, I-11) — progetto» (parte «Ripresa all'aggancio») e `../architettura/piattaforme.md` § «Rimandi dal kickoff del 30/11 (Android)».
Rischi R118…R121 in `../99-rischi-e-fallback.md`. Nessuna migrazione. Chiave nuova `resumeDevices` (indirizzi Bluetooth scelti, **in `kDeviceBoundKeys`**).
Codice: `MainActivity.kt` (`AudioDeviceCallback`, ascoltatore A2DP, canale `codecore/audio`), `lib/services/audio/bluetooth_outputs.dart` (`fetchBluetoothOutputs`, D-201), `output_route.dart` (`outputRoute`),
`codecore_audio_handler.dart` (`restore` :549, `play`, `jamActive`), `takeLaunchTarget` (R94), `AndroidManifest.xml`, `CodecoreApp`.
**Verifica sul telefono** (non si dà per scontato): Mi A3 (`0d7ae9df206e`, Android 11, non ha `startObservingDevicePresence`) e Redmi Note 9 Pro (`8bbad1cd`, solo l'app, mai i file presenti, D-502); cuffie JBL, volume 0 sempre, «pausa a volume zero» spenta (vedi `.claude/obiettivo.md` e le note di memoria sui telefoni di prova); ogni comando passa da `~/.claude/scripts/device.sh`, mai un PIN nei comandi.

## Task
- [x] 176.1 Verifica della pausa allo stacco (R-343) prima di scrivere codice
  - File: nessuno se la pausa c'è già; altrimenti un ricevitore `ACTION_AUDIO_BECOMING_NOISY` in `codecore_audio_handler.dart` (o in `lib/services/audio/`) con test del gestore.
  - Passi: 1) sul Mi A3 con le JBL collegate, riproduzione a volume 0 e stacco (disconnessione Bluetooth da `device.sh`/adb), poi lettura dello stato di riproduzione con `dumpsys media_session`; 2) idem sul Redmi; 3) solo se la riproduzione continua, aggiungere il ricevitore con test (R120, motore a dissolvenza);
    4) scrivere l'esito nelle «Note di deviazione».
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio` (solo se si è scritto codice) + `flutter analyze`
  - Fatto quando: esito della prova adb scritto nelle note (pausa presente / aggiunta); se è stato scritto codice, test del gestore verde e prova adb ripetuta con pausa allo stacco (R-343).
- [x] 176.2 Elenco dei dispositivi e impostazione «Riprendi quando si collega»
  - File: `MainActivity.kt` (l'ascoltatore A2DP manda anche `bluetoothConnected {address, name}` su `codecore/audio`), `bluetooth_outputs.dart`, chiave `resumeDevices` in `kDeviceBoundKeys` e nelle impostazioni, riga di impostazione con elenco dei Bluetooth visti e interruttore per ciascuno
    (chiede `BLUETOOTH_CONNECT` se manca, D-201), test nuovo `test/ui/resume_settings_test.dart` con canale finto.
  - Passi: 1) evento di collegamento sul canale; 2) elenco dei dispositivi A2DP abbinati da `fetchBluetoothOutputs()`; 3) interruttori salvati per indirizzo; 4) `resumeDevices` non entra nel backup né nel sync.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/resume_settings_test.dart test/services/audio test/services/backup test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: test widget verdi: elenco con i dispositivi del canale finto, interruttori salvati per indirizzo (R-339); zip del backup senza `resumeDevices`.
- [x] 176.3 Ripresa con l'app viva
  - File: nuovo `lib/services/audio/resume_on_connect.dart` (puro, con canale e orologio finti), provider avviato da `CodecoreApp`, uso di `outputRoute` e dello stato del gestore (`playing`, `jamActive`, coda), test nuovo `test/services/audio/resume_on_connect_test.dart`.
  - Passi: 1) evento di un indirizzo in `resumeDevices` → attesa che l'uscita diventi Bluetooth (max 5 s, R118) → se `!playing && !jamActive && queue.isNotEmpty` → `handler.play()` sulla coda già ripristinata da `restore` alla posizione salvata; 2) nessun `playFromList`: la coda non cambia;
    3) indirizzo non scelto → nessuna azione.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio/resume_on_connect_test.dart test/services/audio` + `flutter analyze`
  - Fatto quando: test verdi: evento di collegamento → `play()` alla posizione salvata (R-340); in riproduzione / Jam attiva / coda vuota → nessun `play()` (R-342); uscita che non diventa Bluetooth entro 5 s → nessun `play()`.
- [x] 176.4 App chiusa: ricevitore nel manifest e notifica «Riprendi»
  - File: nuovo `android/.../ResumeReceiver.kt` (dichiarato nel manifest per `BluetoothDevice.ACTION_ACL_CONNECTED`, componente abilitato solo con l'impostazione accesa via `PackageManager.setComponentEnabledSetting`, filtro sugli indirizzi scelti prima di ogni lavoro, R121),
    `AndroidManifest.xml`, notifica «<nome> collegato · Riprendi» il cui tocco apre l'app con un extra letto come `takeLaunchTarget` (R94) e poi `play()`, test dell'intent in Dart per l'extra.
  - Passi: 1) mai un `play()` nudo dal ricevitore (Android 15: fuoco audio negato senza primo piano); 2) notifica solo per indirizzi scelti e a coda non vuota; 3) prova adb con `am broadcast` e poi con le cuffie JBL reali, app chiusa; 4) niente notifica se sta già suonando.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio test/providers` + `flutter analyze` + prova adb (app chiusa, cuffie JBL collegate → notifica; tocco → musica ripresa)
  - Fatto quando: intent finto → notifica con nome e azione, indirizzo non scelto → niente (R-341, parte notifica); prova adb riuscita su almeno un telefono e scritta nelle note.
- [x] 176.5 Ripresa automatica con l'associazione di sistema (CompanionDeviceManager)
  - File: nuovo `android/.../CompanionResume.kt` (associazione per dispositivo dall'impostazione, `CompanionDeviceService.onDeviceAppeared` che avvia il servizio in primo piano `mediaPlayback` e il motore con la coda salvata; API 31+), `AndroidManifest.xml`
    (`uses-feature android.software.companion_device_setup` non obbligatoria, permesso `REQUEST_COMPANION_START_FOREGROUND_SERVICES_FROM_BACKGROUND`), interruttore «Riprendi da solo» nella riga di impostazione.
  - Passi: 1) API < 31 o rifiuto → resta solo la notifica di 176.4 (R119); 2) verifica sul Redmi e sul Mi A3 (Android 11: non supportata, la voce non compare); 3) se Android nega l'avvio dal background sul telefono di prova, tenere solo la notifica e scriverlo nelle deviazioni, senza aggirare.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/resume_settings_test.dart` + `flutter analyze` + prova adb
  - Fatto quando: prova adb scritta nelle note: «parte da solo» oppure «solo notifica, motivo»; su API < 31 la voce non compare e nessuna eccezione (R-341, parte associazione).
- [x] 176.6 Testi, accessibilità e documento d'area
  - File: ARB in `lib/l10n/` (it/en/de/es/fr/pt) per impostazione, interruttori e notifica (la notifica da `strings` Android localizzate come le altre), semantiche, test `test/ui/talkback_labels_test.dart`,
    `../architettura/riproduzione-e-coda.md` (parte «Ripresa all'aggancio» da «progetto» a costruito, con l'esito delle verifiche), `../architettura/piattaforme.md` (ricevitore e permessi, esito del Companion), `../feature/feature-offline-e-ripresa.md` (colonna «Fase» per R-339…R-343, R-344 completo con la 175).
  - Passi: 1) chiavi in sei lingue; 2) etichette TalkBack su impostazioni, interruttori e notifica; 3) spunte e documenti.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/talkback_labels_test.dart test/ui/resume_settings_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: chiavi in sei lingue e semantiche verificate (R-344); R-339…R-343 con la fase 176 e le verifiche del telefono riportate nei documenti.

## Criteri di fine fase
- Test mirati verdi e CI verde; prova adb con le cuffie JBL sul Mi A3 e sul Redmi (volume 0): ripresa con app viva, notifica ad app chiusa, pausa allo stacco.
- Niente ripresa se suona già, in Jam o a coda vuota.

## Tocca a te
Confermare a orecchio, con le tue cuffie o l'auto, che la ripresa non parte nel momento sbagliato (R118) e, se compare, accettare una volta la richiesta di associazione di sistema del dispositivo (solo l'utente può toccare la finestra di Android sul telefono vero).
Sul Redmi Note 9 Pro (non provato): ripresa con l'app viva, notifica ad app chiusa con un tocco vero dalla tendina, e, se disponibile (Android 12+), la finestra di associazione di «Riprendi da solo».

## Note di deviazione
- 176.1, Mi A3 (Android 11, JBL Tune 720BT): la pausa allo stacco c'è già: `media_session` da stato 3 a 2 in 1–3 s, uscita sull'altoparlante; nessun codice aggiunto. Stacco da Impostazioni › Dispositivi connessi (`svc bluetooth disable` è rifiutato su questo telefono).
- 176.3, app viva sul Mi A3: ricollegando le JBL la riproduzione è ripartita (state=3) e il ricevitore non ha mostrato notifiche.
- 176.4, app chiusa (processo ucciso con `am crash`, perché un'app fermata a forza non riceve broadcast): riconnessione → dopo 6 s notifica «JBL Tune 720BT collegato / Tocca per riprendere la musica»; il tocco è stato simulato con lo stesso intent (`am start … --es codecore.target resume`) → ripresa alla posizione salvata (138 s). Il tocco vero dalla tendina non è stato provato.
- 176.5, Companion: non verificabile sul Mi A3 (Android 11, API 30): l'interruttore non compare; codice compilato, mai provato su un telefono.
- Redmi Note 9 Pro non provato (usato da un'altra chat): le sue prove vanno in «Tocca a te».
- Nessun filtro «pausa manuale recente»: una riconnessione Bluetooth dopo una pausa manuale riprende la riproduzione, come descrivono R-340/R-342; accettato.
- Il testo della notifica è fatto di due stringhe («<nome> collegato» + «Tocca per riprendere la musica») e non ha pulsante d'azione.
